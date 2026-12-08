import { Box, Button, Section } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  TransferAmount: number;
  CurrentLabel: string;
  CurrentTag: string;
};

export const Hermetic = (props) => {
  const { act, data } = useBackend<Data>();
  const { TransferAmount, CurrentLabel, CurrentTag } =
    data;
  return (
    <Window width={300} height={375}>
      <Section fill>
        <Box>
          <Button m={2} onClick={() => act('ChangeLabel')}>
            Change Label
          </Button>
          <Box ml={2}>
            <b>Current label: </b>
            {CurrentLabel}
          </Box>
          <Button m={2} onClick={() => act('ChangeTag')}>
            Change Tag
          </Button>
          <Box ml={2}>
            <b>Current tag: </b>
            {CurrentTag}
          </Box>
          <Button m={2} onClick={() => act('SetTransferAmount')}>
            Set Transfer Amount
          </Button>
          <Box ml={2}>
            <b>Current transfer amount: </b>
            {TransferAmount}
          </Box>
          <Button color={'red'} m={2} onClick={() => act('EmptyBottle')}>
            Empty Contents
          </Button>
        </Box>
      </Section>
    </Window>
  );
};
